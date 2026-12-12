// Flies: bluebottles that find whatever has landed and smells, circle it in loops and lazy figures of eight, land on it
// a while to rub their hands, and scatter when something thumps down near them. One swarm keeps them all, and one
// quiet buzz, louder the more of them are about.

class Fly
{
    Vec2 at, velocity;
    int home = -1;             // which of the swarm's places it wants, or -1 for none: it wanders off
    float orbit;               // how far from its place it circles
    float phase, rate;         // round its place
    float sitting = 0;         // seconds left sat on its place
    float sitAgain;            // until it next sits
    float scared = 0;          // flies hard away while this lasts
    float size;
    float flap;
    bool gone = false;
}

class Swarm
{
    array<Fly@> flies;
    array<Vec2> places;        // what they want, set again each frame by the game
    array<float> pulls;        // how many flies each place wants
    array<bool> used;
    Samples@ hum;
    Voice voice;
    float loud = 0;
    float time = 0;
    Vec2 enterFrom(-80, 200);  // where new ones come in from
    Vec2 viewAt(0, 0), viewSize(1280, 720);   // what is on screen: only flies there are heard, and those leaving go
    float most = 24;

    // Starts the places again for this frame: then place() each of them.
    void clearPlaces()
    {
        places.resize(0);
        pulls.resize(0);
    }

    // Something that smells: how many flies it wants.
    void place(const Vec2 &in at, float wants)
    {
        places.insertLast(at);
        pulls.insertLast(wants);
    }

    // A thump: those near go off fast, and come back later.
    void scare(const Vec2 &in at, float radius)
    {
        for (uint i = 0; i < flies.length(); i++)
        {
            Fly@ f = flies[i];
            Vec2 away = f.at - at;
            float d = away.length();
            if (d > radius) continue;
            away = d > 0.01f ? away / d : Vec2(random(-1, 1), -1);
            f.velocity = (away + Vec2(random(-0.4f, 0.4f), -0.6f)) * random(400, 650);
            f.scared = random(0.6f, 1.2f);
            f.sitting = 0;
            f.sitAgain = random(2, 5);
        }
    }

    void clearAll()
    {
        flies.resize(0);
        places.resize(0);
        pulls.resize(0);
    }

    Fly@ spawn(int home)
    {
        Fly f;
        f.at = enterFrom + Vec2(random(-40, 40), random(-120, 120));
        f.velocity = Vec2(random(120, 220), random(-60, 60));
        f.home = home;
        f.orbit = random(18, 46);
        f.phase = random(0, 6.283f);
        f.rate = random(2.5f, 5) * (random() < 0.5f ? -1.0f : 1.0f);
        f.sitAgain = random(1.5f, 5);
        f.size = random(0.85f, 1.15f);
        f.flap = random(0, 10);
        flies.insertLast(f);
        return f;
    }

    void update(float dt)
    {
        time += dt;
        // How many each place has, and new ones come for the places that want more: one at a time, now and then.
        array<int> have(places.length(), 0);
        for (uint i = 0; i < flies.length(); i++)
        {
            Fly@ f = flies[i];
            if (f.home >= int(places.length())) f.home = -1;
            if (f.home >= 0) have[uint(f.home)]++;
        }
        for (uint p = 0; p < places.length(); p++)
        {
            // Too many for what is left: the extra wander off.
            if (float(have[p]) > pulls[p])
                for (uint i = 0; i < flies.length() && float(have[p]) > pulls[p]; i++)
                    if (flies[i].home == int(p)) { flies[i].home = -1; have[p]--; }
            if (float(have[p]) + 0.5f < pulls[p] && float(flies.length()) < most)
            {
                // A wanderer nearby takes it first; else a new one flies in, now and then.
                bool taken = false;
                for (uint i = 0; i < flies.length() && !taken; i++)
                    if (flies[i].home < 0 && !flies[i].gone) { flies[i].home = int(p); taken = true; }
                if (!taken && random() < dt * 1.2f) spawn(int(p));
            }
        }

        int flying = 0;
        for (uint i = 0; i < flies.length(); i++)
        {
            Fly@ f = flies[i];
            f.flap += dt * 90;
            f.scared = max(0.0f, f.scared - dt);
            Vec2 want;
            if (f.home >= 0 && f.scared <= 0)
            {
                Vec2 home = places[uint(f.home)];
                if (f.sitting > 0)
                {
                    // Sat on it, rubbing its hands, until it takes off again.
                    f.sitting -= dt;
                    Vec2 seat = home + Vec2(cos(f.phase) * 10, -6);
                    f.at += (seat - f.at) * min(1.0f, dt * 10);
                    f.velocity = Vec2();
                    if (f.sitting <= 0) { f.sitAgain = random(2, 6); f.velocity = Vec2(random(-80, 80), -160); }
                    continue;
                }
                f.sitAgain -= dt;
                f.phase += f.rate * dt;
                // Loops round it, tilted, with a figure of eight now and then.
                want = home + Vec2(cos(f.phase) * f.orbit * 1.4f, sin(f.phase * 2) * f.orbit * 0.45f - f.orbit * 0.6f - 12);
                if (f.sitAgain <= 0 && (f.at - home).length() < f.orbit * 2)
                {
                    want = home + Vec2(0, -6);
                    if ((f.at - want).length() < 8) { f.sitting = random(1.2f, 3.5f); continue; }
                }
                Vec2 steer = (want - f.at) * 7 - f.velocity * 1.6f;
                f.velocity += steer * dt;
            }
            else if (f.scared <= 0)
            {
                // Nowhere to be: off up and away, gone once it is off the screen.
                f.velocity += Vec2(-0.6f, -0.8f) * 500 * dt;
            }
            if (f.home < 0 && !onScreen(f.at, 30)) f.gone = true;
            // A jitter that makes it a fly.
            f.velocity += Vec2(random(-1, 1), random(-1, 1)) * 900 * dt;
            float speed = f.velocity.length();
            float top = f.scared > 0 ? 700.0f : 340.0f;
            if (speed > top) f.velocity = f.velocity * (top / speed);
            f.at += f.velocity * dt;
            if (onScreen(f.at, 0)) flying++;
        }
        for (int i = int(flies.length()) - 1; i >= 0; i--)
            if (flies[uint(i)].gone) flies.removeAt(uint(i));

        // The buzz: a loop, louder with more of them up and about.
        float want = min(1.0f, float(flying) / 5.0f) * 0.12f;
        loud += (want - loud) * min(1.0f, dt * 3);
        if (hum !is null)
        {
            if (!voice.playing && loud > 0.005f) voice = hum.play(0, 0, 1, true);
            if (voice.playing)
            {
                voice.fade(loud, 0.1f);
                voice.pitch = 1 + 0.06f * sin(time * 1.7f) + 0.03f * sin(time * 5.3f);
            }
        }
    }

    // Whether a place is on the screen, or within a margin outside it.
    bool onScreen(const Vec2 &in at, float margin)
    {
        return at.x > viewAt.x - margin && at.y > viewAt.y - margin && at.x < viewAt.x + viewSize.x + margin &&
               at.y < viewAt.y + viewSize.y + margin;
    }

    void stop()
    {
        if (voice.playing) voice.stop(0.2f);
    }

    // Each fly: a dark shining body, blue-green on its back, big red eyes, and wings blurred as they beat.
    void draw(Canvas@ c)
    {
        for (uint i = 0; i < flies.length(); i++)
        {
            Fly@ f = flies[i];
            float s = f.size;
            bool sat = f.sitting > 0;
            float lean = sat ? 0.0f : clamp(f.velocity.x / 300, -1, 1) * 25;
            c.push();
            c.translate(f.at.x, f.at.y);
            c.rotate(lean);
            c.scale(s, s);
            // A soft shadow of a blur where it has been.
            if (!sat)
                c.ellipse(-f.velocity.x * 0.012f, -f.velocity.y * 0.012f, 6, 4, Color(0.1f, 0.12f, 0.12f, 0.18f));
            // Wings: blurred fans while flying, folded back when sat.
            if (sat)
            {
                c.ellipse(-4, -3, 6, 2.6f, Color(0.85f, 0.95f, 1, 0.75f));
                c.ellipse(-3, -1, 6, 2.6f, Color(0.85f, 0.95f, 1, 0.6f));
            }
            else
            {
                float beat = sin(f.flap);
                c.ellipse(-2, -5 - beat * 2.5f, 6.5f, 3.2f, Color(0.9f, 0.97f, 1, 0.55f));
                c.ellipse(2, -5 + beat * 2.5f, 6.5f, 3.2f, Color(0.9f, 0.97f, 1, 0.55f));
                c.ellipse(0, -5, 8.5f, 1.4f, Color(1, 1, 1, 0.25f));
            }
            c.ellipse(0, 0, 5.4f, 4.4f, Art::Ink);
            c.ellipse(-0.6f, -0.4f, 4.3f, 3.4f, Color(0.12f, 0.3f, 0.32f));
            c.ellipse(-1.4f, -1.6f, 2.2f, 1.2f, Color(0.5f, 0.85f, 0.8f, 0.8f));
            // Head and eyes, towards where it goes.
            float face = f.velocity.x < -5 ? -1.0f : 1.0f;
            c.circle(face * 4.4f, -0.4f, 2.8f, Art::Ink);
            c.circle(face * 5.2f, -1.2f, 1.7f, Color(0.85f, 0.15f, 0.12f));
            c.circle(face * 5.6f, -1.7f, 0.6f, Color(1, 0.7f, 0.6f));
            // Legs dangling, or rubbing its hands when sat.
            if (sat)
            {
                float rub = sin(time * 22 + f.phase) * 1.2f;
                c.line(face * 2.5f, 3, face * (4.5f + rub), 5, 0.9f, Art::Ink);
                c.line(face * 2, 3, face * (4 - rub), 5.4f, 0.9f, Art::Ink);
                c.line(-1, 3.4f, -2.5f, 5.6f, 0.9f, Art::Ink);
            }
            else
            {
                c.line(-1, 3.6f, -2, 6.4f, 0.8f, Art::Ink);
                c.line(1, 3.6f, 1.4f, 6.6f, 0.8f, Art::Ink);
            }
            c.pop();
        }
    }
}
