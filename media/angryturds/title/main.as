// Angry Turds: the title screen, as an arcade's attract mode. The logo drops in letter by letter over a turning
// sunburst; Big Brown bounces, the Nuggets jostle, a Scrubbie quakes. It goes round the title, the Top Poopers and Meet
// the Turds until someone presses start: a coin drops, and the whole picture is flushed away into the game.
//
// Accept, Start, Space or a click: start. Left and right: turn the pages. -- autoplay starts by itself after a while.

#include "shared:noises.as"
#include "shared:art.as"

class Fly
{
    Vec2 at;
    float angle, speed, turn;
}

class TitleScreen : Screen
{
    Font@ pixel = Assets::font("shared:font/chunky.fnt", 24);
    Font@ tiny = Assets::font("shared:font/chunky.fnt", 14);
    Font@ plain = Assets::font("engine:freesans.sfn", 20);

    float time = 0;             // since it opened
    float pageTime = 0;         // since this page began
    int page = 0;               // 0 the title, 1 Top Poopers, 2 Meet the Turds
    int Pages = 3;
    float leaving = -1;         // the flush away, 0 to 1; below 0 not yet
    int credits = 0;
    bool autoplay = false;
    int best = 0;
    array<Fly> flies;
    Samples@ coin, flushing, blip, melody, bass, boing;
    Voice music, music2;
    bool playing = false;
    float hop = 0, hopSpeed = 0;     // Big Brown's bounce
    float squash = 0;
    float lastLand = 0;

    void onEnter()
    {
        array<string>@ given = System::arguments;
        for (uint i = 0; i < given.length(); i++) autoplay = autoplay || given[i] == "autoplay";
        for (int i = 0; i < 4; i++) best += parseInt(Save::get("best" + i, "0"));
        for (int i = 0; i < 2; i++)
        {
            Fly f;
            f.at = Vec2(random(300, 900), random(150, 300));
            f.angle = random(0, 360);
            f.speed = random(180, 260);
            f.turn = random(-300, 300);
            flies.insertLast(f);
        }
        Samples@ quiet = Samples(64);
        @coin = @flushing = @blip = @melody = @bass = @boing = quiet;
        start(Coroutine(this.makeSounds));
        Input::wantsPointer = true;
    }

    // A bouncy tune of its own, a coin, a blip: made a piece at a time, as each is a lot of sums.
    void makeSounds()
    {
        array<float> coinNotes = { 988, 1319 }, blipNotes = { 660 }, boingNotes = { 196, 262, 330 };
        @coin = Noises::tune(coinNotes, 0.07f, 0.3f, 0.5f); nextUpdate();
        @blip = Noises::tune(blipNotes, 0.05f, 0.06f, 0.25f); nextUpdate();
        @boing = Noises::tune(boingNotes, 0.03f, 0.08f, 0.3f); nextUpdate();
        @flushing = Noises::flush(); nextUpdate();
        array<float> tune = { 659.3f, 784, 659.3f, 523.3f, 587.3f, 587.3f, 493.9f, 392, 523.3f, 659.3f, 784, 880, 784, 659.3f, 587.3f, 523.3f,
                              659.3f, 784, 659.3f, 523.3f, 587.3f, 698.5f, 659.3f, 587.3f, 523.3f, 493.9f, 440, 493.9f, 523.3f, 392, 523.3f, 523.3f };
        @melody = Noises::tune(tune, 0.13f, 0.13f, 0.5f); nextUpdate();
        array<float> low = { 130.8f, 98, 130.8f, 98, 110, 82.4f, 87.3f, 98, 130.8f, 98, 130.8f, 98, 87.3f, 98, 130.8f, 130.8f };
        @bass = Noises::tune(low, 0.26f, 0.26f, 0.25f); nextUpdate();
        music = melody.play(0.45f, 0, 1, true);
        music2 = bass.play(0.5f, 0, 1, true);
        playing = true;
    }

    void update(float dt)
    {
        time += dt;
        pageTime += dt;
        if (leaving >= 0)
        {
            leaving += dt / 1.3f;
            if (leaving >= 1)
            {
                music.stop();
                music2.stop();
                Screens::replace("main");
            }
            return;
        }
        bool go = Input::pressed("accept") || Input::pressed("fire") || Input::keyPressed("Space") || Input::keyPressed("Enter")
               || (Input::hasMouse && Input::mousePressed(0)) || (autoplay && time > 9);
        if (go && time > 0.6f)
        {
            credits++;
            coin.play(0.8f);
            leaving = 0;
            flushing.play(0.9f);
            return;
        }
        if (Input::pressed("right")) { page = (page + 1) % Pages; pageTime = 0; blip.play(0.5f); }
        if (Input::pressed("left")) { page = (page + Pages - 1) % Pages; pageTime = 0; blip.play(0.5f); }
        if (pageTime > (page == 0 ? 11.0f : 8.0f)) { page = (page + 1) % Pages; pageTime = 0; }

        // Big Brown bounces: up, down, squash on landing.
        hopSpeed += 2600 * dt;
        hop += hopSpeed * dt;
        if (hop > 0)
        {
            hop = 0;
            hopSpeed = -random(620, 820);
            squash = 1;
            if (time > 1.5f && page == 0 && time - lastLand > 0.3f) boing.play(0.25f, 0, random(0.9f, 1.1f));
            lastLand = time;
        }
        squash = max(0.0f, squash - dt * 4);

        for (uint i = 0; i < flies.length(); i++)
        {
            Fly@ f = flies[i];
            f.angle += f.turn * dt;
            if (random() < dt * 1.5f) f.turn = random(-400, 400);
            // Kept near the logo's middle.
            Vec2 home = Vec2(640, 250) - f.at;
            float want = atan2(home.y, home.x) * 180 / 3.14159f;
            float off = want - f.angle;
            while (off > 180) off -= 360;
            while (off < -180) off += 360;
            f.angle += off * dt * (home.length() > 300 ? 3.0f : 0.4f);
            float a = f.angle * 3.14159f / 180;
            f.at += Vec2(cos(a), sin(a)) * f.speed * dt;
        }
    }

    // ------------------------------------------------------------------ drawing

    void draw(Canvas@ c)
    {
        c.design(1280, 720);
        c.push();
        if (leaving >= 0)
        {
            // Flushed: round and round, smaller and smaller, into the plughole.
            float t = leaving * leaving;
            c.rect(0, 0, 1280, 720, Color(0.1f, 0.25f, 0.4f));
            c.translate(640, 380);
            c.rotate(t * 540);
            c.scale(1 - t * 0.98f, 1 - t * 0.98f);
            c.translate(-640, -380);
        }
        background(c);
        if (page == 0) stage(c);
        else if (page == 1) topPoopers(c);
        else roster(c);
        logo(c);
        for (uint i = 0; i < flies.length(); i++) fly(c, flies[i]);
        c.pop();
        if (leaving >= 0) swirl(c);
        topBar(c);
        bottom(c);
        Art::vignette(c, 0.45f);
    }

    void background(Canvas@ c)
    {
        c.gradient(0, 0, 1280, 720, Color(1, 0.86f, 0.45f), Color(1, 0.7f, 0.3f));
        Art::sunburst(c, 640, 250, 1150, 20, time * 6, Color(1, 0.93f, 0.62f), Color(1, 0.8f, 0.38f));
        // The floor of the stage: tiles going away, edged, and a rim of light.
        float floorTop = 590;
        c.rect(0, floorTop, 1280, 130, Color(0.18f, 0.36f, 0.48f));
        for (int row = 0; row < 4; row++)
        {
            float y0 = floorTop + float(row * row) * 9 + float(row) * 12, y1 = floorTop + float((row + 1) * (row + 1)) * 9 + float(row + 1) * 12;
            for (int k = -12; k <= 12; k++)
            {
                if ((k + row) % 2 == 0) continue;
                float spread0 = 1 + float(row) * 0.18f, spread1 = 1 + float(row + 1) * 0.18f;
                array<Vec2> tile = { Vec2(640 + float(k) * 60 * spread0, y0), Vec2(640 + float(k + 1) * 60 * spread0, y0),
                                     Vec2(640 + float(k + 1) * 60 * spread1, y1), Vec2(640 + float(k) * 60 * spread1, y1) };
                c.polygon(tile, Color(0.26f, 0.5f, 0.62f));
            }
        }
        c.rect(0, floorTop - 6, 1280, 8, Art::Ink);
        c.rect(0, floorTop - 4, 1280, 3, Color(0.55f, 0.85f, 0.95f));
    }

    // The logo: ANGRY in plunger red over TURDS in brown, each letter dropped in on its own and bobbing after.
    void logo(Canvas@ c)
    {
        float settle = clamp((time - 0.2f) / 1.2f, 0, 1);
        string top = "ANGRY", under = "TURDS";
        float topSize = 78, underSize = 128;
        // Stink rising off TURDS.
        for (int k = 0; k < 5; k++)
        {
            float t = fraction(time * 0.35f + float(k) / 5.0f);
            float x = 400 + float(k) * 120 + sin(time * 2 + float(k)) * 10;
            array<Vec2> wisp;
            for (int s = 0; s < 8; s++)
            {
                float u = float(s) / 7;
                wisp.insertLast(Vec2(x + sin(u * 6 + time * 4 + float(k)) * 9, 190 - t * 90 - u * 40));
            }
            c.polyline(wisp, 5, Color(0.45f, 0.7f, 0.15f, 0.55f * sin(t * 3.14159f)));
        }
        lettersDropping(c, top, 640, 78, topSize, Art::Plunger, Art::PlungerLight, 0, settle);
        lettersDropping(c, under, 640, 162, underSize, Art::Poo, Color(0.8f, 0.58f, 0.32f), 5, settle);
        // A twinkle that hops about the logo.
        float s = fraction(time * 0.7f);
        int which = int(time * 0.7f) % 4;
        array<Vec2> spots = { Vec2(380, 60), Vec2(905, 170), Vec2(455, 290), Vec2(850, 52) };
        Art::sparkle(c, spots[which].x, spots[which].y, 22 * sin(s * 3.14159f), Color(1, 1, 0.85f, 0.95f));
        // The tagline.
        if (page == 0)
            Art::pixels(c, pixel, "THE SLINGSHOT GAME THAT HITS THE FAN!", 640, 330, Art::Cream, AlignCenter, 3);
    }

    // Letters that fall in one after another from above, squash on landing and then bob.
    void lettersDropping(Canvas@ c, const string &in text, float x, float y, float size, const Color &in fill, const Color &in light, int first, float settle)
    {
        float w = Art::lettersWidth(text, size);
        float along = x - w * 0.5f;
        for (uint i = 0; i < text.length(); i++)
        {
            string ch = text.substr(i, 1);
            float start = 0.15f + float(first + int(i)) * 0.09f;
            float t = clamp((time - start) / 0.45f, 0, 1);
            // Down with a bounce: past its place, back up, and settled.
            float fall = t < 0.7f ? 1 - (t / 0.7f) * (t / 0.7f) : -0.12f * sin((t - 0.7f) / 0.3f * 3.14159f);
            float bob = time > 2 ? sin(time * 3 - float(first + int(i)) * 0.6f) * 4 : 0;
            float landed = t >= 0.7f && t < 1 ? sin((t - 0.7f) / 0.3f * 3.14159f) : 0;
            c.push();
            c.translate(along + Art::advance(ch) * size / 20, y + size);
            c.scale(1 + landed * 0.18f, 1 - landed * 0.2f);
            c.rotate(sin(time * 2.2f + float(i)) * 2.5f);
            c.translate(-(along + Art::advance(ch) * size / 20), -(y + size));
            if (t > 0)
                Art::letters(c, ch, along, y - fall * 500 + bob, size, fill, light, Art::Ink, AlignLeft);
            c.pop();
            along += Art::advance(ch) * size / 10;
        }
    }

    void shadow(Canvas@ c, float x, float w)
    {
        c.ellipse(x, 600, w, w * 0.18f, Color(0.05f, 0.1f, 0.18f, 0.45f));
    }

    // The title page: Big Brown bouncing, the Nuggets, a frightened Scrubbie and the golden turd on a plinth.
    void stage(Canvas@ c)
    {
        float r = 80;
        float up = -hop;
        float s = squash * squash;
        // Big Brown, squashed as it lands and stretched as it goes up.
        float stretch = clamp(-hopSpeed / 2600, -0.3f, 0.3f);
        shadow(c, 470, r * (1.1f - up / 600));
        c.push();
        c.translate(470, 598 - up);
        c.scale(1 + s * 0.3f - stretch * 0.25f, 1 - s * 0.3f + stretch * 0.25f);
        Art::turd(c, Vec2(0, -r * 0.95f), sin(time * 4) * 4, r, BigBrown, up > 60 ? 1.0f : 0.0f, Vec2(1, -0.3f), time);
        c.pop();
        // The Nuggets, jostling.
        for (int k = 0; k < 3; k++)
        {
            float x = 200 + float(k) * 62, jig = abs(sin(time * 6 + float(k) * 1.3f)) * 14;
            shadow(c, x, 30);
            Art::turd(c, Vec2(x, 598 - 30 - jig), sin(time * 5 + float(k)) * 8, 30, Nugget, k == 1 ? 1.0f : 0.0f, Vec2(1, 0), time);
        }
        // A Scrubbie, quaking at Big Brown.
        float quake = sin(time * 40) * 2.5f;
        shadow(c, 820, 50);
        Art::scrubbie(c, Vec2(820 + quake, 598 - 50), 50, -8 + sin(time * 3) * 4, up > 40 ? 1.0f : 0.0f, Vec2(-1, 0), time);
        // The golden turd on a plinth, glinting.
        shadow(c, 1060, 70);
        c.roundRect(1000, 520, 120, 80, 10, Art::Ink);
        c.roundRect(1004, 524, 112, 72, 8, Color(0.55f, 0.2f, 0.45f));
        c.roundRect(1004, 524, 112, 16, 8, Color(0.75f, 0.35f, 0.65f));
        c.push();
        c.translate(1060, 480 + sin(time * 2) * 6);
        Art::sunburst(c, 0, 0, 70, 10, -time * 40, Color(1, 1, 0.7f, 0.45f), Color(1, 1, 0.7f, 0));
        Art::gold(c, 36);
        c.pop();
        Art::sparkle(c, 1040 + sin(time * 3) * 20, 450, 10 + 6 * sin(time * 7), Color(1, 1, 0.8f));
        Art::pixels(c, tiny, "FIND THE GOLDEN TURD!", 1060, 610, Art::Gold, AlignCenter, 2);
    }

    // Who has the best scores: the made-up greats of the game, and you among them.
    void topPoopers(Canvas@ c)
    {
        float t = smooth(clamp(pageTime / 0.4f, 0, 1));
        c.push();
        c.translate((1 - t) * 1280, 0);
        Art::panel(c, 300, 318, 680, 290, Color(0.22f, 0.12f, 0.3f), Color(0.55f, 0.3f, 0.6f));
        Art::letters(c, "TOP POOPERS", 640, 334, 40, Art::Gold, Art::GoldLight, Art::Ink, AlignCenter, 0.4f, time, 0);
        array<string> names = { "GRANDPA LOG", "SKIDMARK", "STICKY RICKY", "BEAN BOMB", "THE FLOATER" };
        array<int> scores = { 120000, 98500, 76000, 54500, 31000 };
        // You, where you would be.
        int you = -1;
        for (uint i = 0; i < scores.length(); i++)
            if (best > scores[i]) { you = int(i); break; }
        if (you < 0 && best > 0) you = int(scores.length());
        if (you >= 0) { names.insertAt(uint(you), "YOU"); scores.insertAt(uint(you), best); }
        array<Color> colors = { Art::Gold, Color(0.85f, 0.88f, 0.95f), Color(0.95f, 0.6f, 0.3f), Art::Cream, Art::Cream, Art::Cream };
        for (uint i = 0; i < 5; i++)
        {
            float y = 400 + float(i) * 38;
            float show = clamp((pageTime - 0.3f - float(i) * 0.12f) / 0.2f, 0, 1);
            if (show <= 0) continue;
            bool mine = int(i) == you;
            if (mine && fraction(time * 2.5f) > 0.5f) continue;
            Color col = mine ? Color(0.5f, 1, 0.4f) : colors[i];
            col.a = show;
            string place = (i == 0 ? "1ST" : i == 1 ? "2ND" : i == 2 ? "3RD" : (i + 1) + "TH");
            Art::pixels(c, pixel, place, 380, y, col, AlignLeft, 2);
            Art::pixels(c, pixel, names[i], 480, y, col, AlignLeft, 2);
            string digits = "" + scores[i];
            while (digits.length() < 6) digits = "0" + digits;
            Art::pixels(c, pixel, digits, 900, y, col, AlignRight, 2);
        }
        c.pop();
    }

    // Meet the Turds: who you throw, and what each does.
    void roster(Canvas@ c)
    {
        float t = smooth(clamp(pageTime / 0.4f, 0, 1));
        c.push();
        c.translate((1 - t) * 1280, 0);
        Art::panel(c, 160, 318, 960, 290, Color(0.1f, 0.24f, 0.32f), Color(0.25f, 0.55f, 0.65f));
        Art::letters(c, "MEET THE TURDS", 640, 334, 40, Art::Cream, Color(1, 1, 1), Art::Ink, AlignCenter, 0.4f, time, 0);
        array<string> names = { "BIG BROWN", "THE NUGGETS", "SKIDMARK", "BEAN BOMB" };
        array<string> what = { "HITS LIKE A BRICK", "CLICK: SPLITS IN 3", "CLICK: SPEEDS UP", "CLICK: GOES OFF" };
        for (int i = 0; i < 4; i++)
        {
            float x = 270 + float(i) * 247;
            float show = clamp((pageTime - 0.3f - float(i) * 0.15f) / 0.25f, 0, 1);
            if (show <= 0) continue;
            float pop = 1 + 0.3f * sin(show * 3.14159f);
            c.push();
            c.translate(x, 500);
            c.scale(pop, pop);
            float bob = sin(time * 4 + float(i)) * 5;
            if (i == 0) Art::turd(c, Vec2(0, bob), 0, 40, BigBrown, 0.8f, Vec2(1, 0), time);
            else if (i == 1) Art::turd(c, Vec2(0, bob), 0, 36, Nuggets, 0.5f, Vec2(1, 0), time);
            else
            {
                // Coming soon: in silhouette, as an arcade teases what is further in.
                c.alpha = 0.9f;
                Art::turd(c, Vec2(0, bob), i == 2 ? -12.0f : 8.0f, 36, BigBrown, 0, Vec2(), time);
                c.ellipse(0, bob - 5, 44, 44, Color(0.08f, 0.15f, 0.2f, 0.85f));
                Art::letters(c, "?", 0, bob - 26, 40, Art::Gold, Art::GoldLight, Art::Ink, AlignCenter, 0.5f, time, 0);
                c.alpha = 1;
            }
            c.pop();
            Art::pixels(c, tiny, names[i], x, 560, Art::Gold, AlignCenter, 2);
            Art::pixels(c, tiny, i < 2 ? what[i] : "COMING SOON", x, 582, Art::Cream, AlignCenter, 2);
        }
        c.pop();
    }

    void fly(Canvas@ c, Fly@ f)
    {
        float flap = sin(time * 80) * 3;
        c.ellipse(f.at.x - 3, f.at.y - 4 - flap, 5, 3, Color(1, 1, 1, 0.75f));
        c.ellipse(f.at.x + 3, f.at.y - 4 + flap, 5, 3, Color(1, 1, 1, 0.75f));
        c.circle(f.at.x, f.at.y, 4, Art::Ink);
        c.circle(f.at.x + 2, f.at.y - 1, 1.3f, Color(0.8f, 0.2f, 0.2f));
    }

    // The arcade's own line along the top: your score, the best, the credits.
    void topBar(Canvas@ c)
    {
        bool blink = fraction(time * 1.6f) < 0.6f;
        if (blink) Art::pixels(c, pixel, "1UP", 120, 14, Color(1, 0.3f, 0.25f), AlignCenter, 2);
        Art::pixels(c, pixel, "000000", 120, 42, Art::Cream, AlignCenter, 2);
        Art::pixels(c, pixel, "HI-SCORE", 640, 14, Color(1, 0.3f, 0.25f), AlignCenter, 2);
        string digits = "" + max(best, 120000);
        while (digits.length() < 6) digits = "0" + digits;
        Art::pixels(c, pixel, digits, 640, 42, Art::Cream, AlignCenter, 2);
        Art::pixels(c, pixel, "CREDIT " + credits, 1160, 28, Art::Cream, AlignCenter, 2);
    }

    // PRESS START on a plate, pulsing; INSERT TURD in turn with it; the small print beneath.
    void bottom(Canvas@ c)
    {
        if (leaving >= 0) return;
        float pulse = 1 + 0.06f * sin(time * 6);
        bool insert = fraction(time / 4) > 0.75f;
        string say = insert ? "INSERT TURD" : (Input::usingPad ? "PRESS START" : "CLICK TO PLAY");
        float w = Art::lettersWidth(say, 40) + 70;
        c.push();
        c.translate(640, 652);
        c.scale(pulse, pulse);
        c.roundRect(-w * 0.5f - 4, -34, w + 8, 68, 34, Art::Ink);
        c.roundRect(-w * 0.5f, -30, w, 60, 30, insert ? Color(0.2f, 0.6f, 0.25f) : Art::Plunger);
        c.roundRect(-w * 0.5f + 10, -26, w - 20, 22, 11, Color(1, 1, 1, 0.22f));
        if (fraction(time * 1.4f) < 0.75f || insert)
            Art::letters(c, say, 0, -20, 40, Art::Cream, Color(1, 1, 1), Art::Ink, AlignCenter, 0.25f, time, 0);
        c.pop();
        Art::pixels(c, tiny, "(C) 2026 FLUSHWORKS   MADE WITH NEXGEN REDUX", 640, 698, Color(0.85f, 0.95f, 1, 0.8f), AlignCenter, 1);
    }

    // Water swirling down the plughole over the picture as it goes.
    void swirl(Canvas@ c)
    {
        float t = leaving;
        for (int k = 0; k < 14; k++)
        {
            float a0 = time * 400 + float(k) * 360 / 14;
            c.arc(640, 380, 120 + float(k % 4) * 110 + t * 300, 20 + t * 40, a0, a0 + 70, Color(0.4f, 0.75f, 0.95f, 0.5f * t));
        }
        c.ring(640, 380, 1400, 2400 * (1 - t), Color(0.05f, 0.12f, 0.2f, t));
        c.circle(640, 380, 1400 * t * t, Color(0.03f, 0.06f, 0.1f, t * t));
    }
}
