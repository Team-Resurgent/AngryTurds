// The Sanitation Squad: making each kind, how each takes a hit, what each does, and the bosses' tricks. Mixed into the
// game screen.

enum Foe { Scrubbie, Bleach, SoapRope, Freshener, Sergeant, Glove, Knight, Dryer, Cistern, Potpourri, Grizzly, Croc, ZeroG,
           Flushington }

mixin class Squad
{
    Foe foeNamed(const string &in name)
    {
        if (name == "bleach") return Bleach;
        if (name == "soaprope") return SoapRope;
        if (name == "freshener") return Freshener;
        if (name == "sergeant") return Sergeant;
        if (name == "glove") return Glove;
        if (name == "knight") return Knight;
        if (name == "dryer") return Dryer;
        if (name == "cistern") return Cistern;
        if (name == "potpourri") return Potpourri;
        if (name == "grizzly") return Grizzly;
        if (name == "croc") return Croc;
        if (name == "zerog") return ZeroG;
        if (name == "flushington") return Flushington;
        return Scrubbie;
    }

    bool isFoe(const string &in name)
    {
        return name == "scrubbie" || name == "bleach" || name == "soaprope" || name == "freshener" || name == "sergeant" ||
               name == "glove" || name == "knight" || name == "dryer" || name == "cistern" || name == "potpourri" ||
               name == "grizzly" || name == "croc" || name == "zerog" || name == "flushington";
    }

    // One of the Squad, standing with its bottom y above the floor, at x.
    Enemy@ enemyOf(Foe foe, float x, float y)
    {
        Enemy e;
        e.foe = foe;
        e.blink = random(1, 4);
        float h = 380;
        e.radius = 22;
        switch (foe)
        {
        case Bleach: e.radius = 24; h = 760; break;
        case SoapRope: e.radius = 22; h = 700; break;
        case Freshener: e.radius = 20; h = 600; break;
        case Sergeant: e.radius = 24; h = 1100; break;
        case Glove: e.radius = 24; h = 760; e.catches = 1; break;
        case Knight: e.radius = 24; h = 700; e.armour = true; break;
        case Dryer: e.radius = 40; h = 1e9f; break;
        case Cistern: e.radius = 50; h = 3; e.boss = true; break;
        case Potpourri: e.radius = 55; h = 4200; e.boss = true; e.cloud = 1; break;
        case Grizzly: e.radius = 60; h = 5200; e.boss = true; break;
        case Croc: e.radius = 60; h = 4; e.boss = true; break;
        case ZeroG: e.radius = 55; h = 4500; e.boss = true; break;
        case Flushington: e.radius = 60; h = 9000; e.boss = true; break;
        }
        e.health = e.most = h;
        float lift = foe == Bleach ? 36.0f : (foe == Knight ? 30.0f : (foe == Sergeant ? 20.0f : e.radius));
        if (foe == Cistern) lift = 120;
        if (foe == Grizzly || foe == Flushington) lift = 70;
        if (foe == Croc) lift = 40;
        @e.body = Scene::spawn(Vec2(x, Ground - y - lift));
        e.home = e.body.position;
        if (foe == Bleach) e.body.box(40, 72);
        else if (foe == Knight) e.body.box(44, 60);
        else if (foe == SoapRope) e.body.box(54, 36);
        else if (foe == Freshener) e.body.box(40, 60);
        else if (foe == Glove) e.body.box(40, 50);
        else if (foe == Dryer) e.body.box(90, 60);
        else if (foe == Croc) e.body.box(200, 70);
        else if (foe == Cistern) e.body.box(150, 240);
        else if (foe == Grizzly) e.body.box(130, 150);
        else if (foe == Flushington) e.body.box(130, 150);
        else e.body.circle(e.radius);
        if (foe == Dryer || foe == Cistern || foe == Croc || foe == Potpourri || foe == ZeroG || foe == Flushington)
            e.body.wall = true;
        else
        {
            e.body.gravity = 1;
            e.body.mass = foe == Grizzly ? 30.0f : (foe == Sergeant ? 1.6f : 0.9f);
            e.body.friction = 0.8f;
        }
        if (foe == Potpourri || foe == ZeroG) e.body.circle(e.radius);
        enemies.insertLast(e);
        return e;
    }

    // A hit on one of the Squad: how much it takes depends on who it is. how: 0 a knock, 1 a bang, 2 a fart.
    void hurtEnemy(Enemy@ e, float damage, const Vec2 &in from, int how)
    {
        if (damage <= 0) return;
        if (e.foe == Dryer) return;
        if (e.foe == Knight && e.armour)
        {
            if (damage > 150)
            {
                e.armour = false;
                Scene::burst("paper", e.body.position, 30);
                popup("UNROLLED!", e.body.position + Vec2(0, -50), Art::Cream, 1);
                rollThud.play(0.7f);
            }
            return;
        }
        if (e.foe == Sergeant && how == 0)
        {
            // Hits must come in square, from the side; glancing ones bounce off his cup.
            Vec2 d = e.body.position - from;
            if (d.lengthSquared() > 1 && abs(d.normalized().y) > 0.55f) damage *= 0.25f;
        }
        if (e.foe == Cistern || e.foe == Croc) return;   // only their weak spots count: see bossHit
        if (e.foe == ZeroG && how == 0)
        {
            // Only his back, on the right, can be hurt.
            if (from.x < e.body.position.x + e.radius * 0.3f) { damage *= 0.1f; if (damage > 30) popup("CLANG!", e.body.position + Vec2(-60, -70), Color(0.8f, 0.85f, 0.9f), 0.9f); }
        }
        if (e.foe == Grizzly && how == 0 && !e.byBlock) damage *= 0.15f;
        if (e.foe == Potpourri && e.cloud > 0.5f && how == 0) damage *= 0.1f;
        e.health -= damage;
        e.hurt = 0.3f;
        if (e.boss) e.shown = 0.6f;
        if (e.foe == Freshener && damage > 80) { Scene::burst("pine", e.body.position, 20); }
        if (e.foe == Bleach && damage > 100 && !e.spilt) spill(e);
    }

    // A Bleach Boy knocked over spills: a puddle on the floor that dissolves turds landing in it.
    void spill(Enemy@ e)
    {
        e.spilt = true;
        Zone z;
        z.kind = ZoneBleach;
        z.x0 = e.body.position.x - 60;
        z.x1 = e.body.position.x + 60;
        z.y0 = Ground - 30;
        z.y1 = Ground + 10;
        zones.insertLast(z);
        Scene::burst("foam", e.body.position, 16);
    }

    // What the Squad and the bosses do each frame.
    void squad(float dt)
    {
        for (uint i = 0; i < enemies.length(); i++)
        {
            Enemy@ e = enemies[i];
            e.timer += dt;
            e.shown = max(0.0f, e.shown - dt);
            if (e.foe == Glove)
            {
                // Catches the first turd that touches it and throws it back.
                e.open = 0.5f + 0.5f * sin(e.timer * 3);
                if (e.catches > 0)
                    for (uint k = 0; k < turds.length(); k++)
                    {
                        Turd@ t = turds[k];
                        if (t.resting || t.thrownBack) continue;
                        if (t.body.position.distance(e.body.position) < e.radius + t.radius + 10)
                        {
                            e.catches--;
                            t.thrownBack = true;
                            t.body.velocity = Vec2(-abs(t.body.velocity.x) * 0.5f - 300, -420);
                            popup("CAUGHT YA!", e.body.position + Vec2(0, -60), Color(1, 0.6f, 0.75f), 1.1f);
                            twang.play(0.6f, 0, 1.4f);
                            break;
                        }
                    }
            }
            else if (e.foe == Dryer)
            {
                if (e.zone !is null) e.on = e.zone.on;
            }
            else if (e.foe == Potpourri)
            {
                // Her cloud blows turds back, unless a Bean Bomb has cleared it.
                if (e.cloudBack > 0) { e.cloudBack -= dt; if (e.cloudBack <= 0) e.cloud = 1; }
                e.body.position = e.home + Vec2(0, sin(e.timer * 1.3f) * 30);
                if (e.cloud > 0.5f)
                    for (uint k = 0; k < turds.length(); k++)
                    {
                        Turd@ t = turds[k];
                        if (t.kind == BeanBomb || t.resting) continue;
                        Vec2 d = t.body.position - e.body.position;
                        if (d.length() < 260 && d.length() > 1) t.body.velocity = t.body.velocity + d.normalized() * 2600 * dt;
                    }
            }
            else if (e.foe == Croc)
            {
                // Opens his mouth every few seconds: the weak spot.
                float cycle = fraction(e.timer / 5);
                e.open = cycle > 0.5f ? sin((cycle - 0.5f) * 2 * 3.14159f) : 0.0f;
                Vec2 mouth = e.body.position + Vec2(110, -10);
                if (e.open > 0.4f)
                    for (int k = int(turds.length()) - 1; k >= 0; k--)
                    {
                        Turd@ t = turds[uint(k)];
                        if (t.body.position.distance(mouth) < 60)
                        {
                            float fill = t.kind == Drop ? 0.09f : 0.4f;
                            e.full += fill;
                            t.body.destroy();
                            turds.removeAt(uint(k));
                            pop.play(0.4f, 0, 0.6f);
                        }
                    }
                if (e.full >= 1 && e.health > 0)
                {
                    e.full = 0;
                    e.health -= 1;
                    e.shown = 1;
                    popup("BUUURP!", e.body.position + Vec2(0, -100), Color(0.7f, 1, 0.3f), 1.6f);
                    farts[6].play(1, 0, 0.45f);
                    blast(e.body.position + Vec2(0, -40), 420, 14000, 1.5f, true);
                }
            }
            else if (e.foe == ZeroG)
            {
                // His hose pulls turds into orbit round him.
                e.body.position = e.home + Vec2(sin(e.timer * 0.7f) * 20, sin(e.timer * 1.1f) * 25);
                for (uint k = 0; k < turds.length(); k++)
                {
                    Turd@ t = turds[k];
                    if (t.resting) continue;
                    Vec2 d = e.body.position - t.body.position;
                    float far = d.length();
                    if (far < 420 && far > 60) t.body.velocity = t.body.velocity + d / far * 900 * dt;
                }
            }
            else if (e.foe == Flushington)
            {
                flushington(e, dt);
            }
            else if (e.foe == Cistern)
            {
                // The flood, once he overflows: water rises over his fort.
                if (e.health <= 0 && waterY > Ground - 200) waterY -= 120 * dt;
            }
        }
    }

    // Lord Flushington's three phases: he flushes the lane, then throws bath bombs, then makes for his pipe.
    void flushington(Enemy@ e, float dt)
    {
        int phase = e.health > e.most * 0.66f ? 1 : (e.health > e.most * 0.33f ? 2 : 3);
        if (phase != e.phase)
        {
            e.phase = phase;
            e.timer = 0;
            array<string> says = { "", "BEHOLD MY FLUSH!", "HAVE A BATH BOMB!", "I SHALL NOT BE FLUSHED!" };
            popup(says[uint(phase)], e.body.position + Vec2(0, -200), Art::Gold, 1.3f);
        }
        if (phase == 1)
        {
            // Every few seconds a flush washes the lane back towards the sling.
            float cycle = fraction(e.timer / 4);
            e.flushing = cycle > 0.75f;
            if (e.flushing)
                for (uint k = 0; k < turds.length(); k++)
                {
                    Turd@ t = turds[k];
                    if (t.body.position.x > anchor.x + 200 && t.body.position.y > Ground - 220)
                        t.body.velocity = t.body.velocity + Vec2(-2200, -200) * dt;
                }
        }
        else if (phase == 2)
        {
            e.flushing = false;
            if (e.timer > 2.5f)
            {
                e.timer = 0;
                // A bath bomb lobbed at the sling.
                Block@ b = block(e.body.position.x - 80, Ground - (e.body.position.y - 100), 30, 30, Bomb, true);
                b.thrown = true;
                Vec2 to = anchor + Vec2(random(60, 250), 0);
                float time = 1.4f;
                Vec2 from = b.body.position;
                b.body.velocity = Vec2((to.x - from.x) / time, (to.y - from.y) / time - 0.5f * gravityNow() * time);
            }
        }
        else
        {
            e.flushing = false;
            // Slides off to the right, to his pipe; if he gets there, he has escaped.
            e.body.position = e.body.position + Vec2(40 * dt, 0);
            if (e.body.position.x > right + 120 && mode != Won && mode != Lost)
            {
                popup("HE ESCAPED DOWN THE PIPE!", e.body.position + Vec2(-300, -200), Color(1, 0.5f, 0.4f), 1.2f);
                queue.resize(0);
                e.escaped = true;
            }
        }
    }

    // Bosses whose weak spot is not themselves: Captain Cistern's float valve, hit three times.
    void bossHits()
    {
        for (uint i = 0; i < enemies.length(); i++)
        {
            Enemy@ e = enemies[i];
            if (e.foe != Cistern || e.valve is null || e.health <= 0) continue;
            if (e.valve.health < e.valveWas - 60 || !e.valve.body.alive)
            {
                e.valveWas = e.valve.health;
                e.health -= 1;
                e.shown = 1;
                e.hurt = 0.4f;
                popup(e.health > 0 ? "GLUG!" : "OVERFLOW!", e.body.position + Vec2(0, -180), Color(0.6f, 0.85f, 1), 1.4f);
                flushing.play(0.7f, 0, 0.8f + 0.2f * e.health);
                if (e.health <= 0)
                {
                    // He floods his own fort: water rises, the Squad drown.
                    if (waterY > 1e8f) { waterY = Ground + 10; waterX0 = e.body.position.x - 500; waterX1 = right + 400; }
                    waterTop = Ground - 260;
                    waterRise = 160;
                    firstShotAt = max(firstShotAt, 0.0f);
                }
                if (!e.valve.body.alive) @e.valve = null;
            }
        }
    }

    // Whether this one counts towards winning: Captain Cistern and the croc are beaten when their health runs out,
    // and are knocked out then.
    void bossDone()
    {
        for (int i = int(enemies.length()) - 1; i >= 0; i--)
        {
            Enemy@ e = enemies[uint(i)];
            if ((e.foe == Cistern && e.health <= 0 && waterY < Ground - 180) || (e.foe == Croc && e.health <= 0))
                knockOut(uint(i));
        }
    }

    // ---------------------------------------------------------------- drawing

    void drawSquad(Canvas@ c, Enemy@ e, float fear, const Vec2 &in toward)
    {
        Vec2 at = e.body.position;
        c.push();
        c.translate(at.x, at.y);
        c.rotate(e.body.rotation);
        Vec2 look = toward.rotated(-e.body.rotation);
        float t = levelTime;
        switch (e.foe)
        {
        case Bleach: Cast::bleachBoy(c, e.radius, fear, look, t); break;
        case SoapRope: Cast::soapRope(c, e.radius, fear, look, t); break;
        case Freshener: Cast::freshener(c, e.radius, fear, look, t); break;
        case Sergeant: Cast::plunger(c, e.radius, fear, look, t); break;
        case Glove: Cast::glove(c, e.radius, fear, look, t, e.open); break;
        case Knight: Cast::knight(c, e.radius, fear, look, t, e.armour); break;
        case Dryer: Cast::dryer(c, 90, 60, e.on, t); break;
        case Cistern: Cast::cistern(c, e.radius, fear, look, t, 1 - e.health / e.most); break;
        case Potpourri: Cast::potpourri(c, e.radius, fear, look, t, e.cloud); break;
        case Grizzly: Cast::grizzly(c, e.radius, fear, look, t); break;
        case Croc: Cast::croc(c, e.radius, fear, look, t, e.open, e.full); break;
        case ZeroG: Cast::zeroG(c, e.radius, fear, look, t); break;
        case Flushington: Cast::flushington(c, e.radius, fear, look, t); break;
        }
        if (e.hurt > 0)
        {
            c.blend = BlendAdd;
            c.circle(0, 0, e.radius * 1.1f, Color(0.6f, 0.1f, 0.1f, e.hurt));
            c.blend = BlendAlpha;
        }
        c.pop();
        if (e.foe == Flushington && e.flushing)
        {
            // The flush rushing down the lane.
            for (int k = 0; k < 12; k++)
            {
                float f = fraction(levelTime * 1.5f + float(k) * 0.083f);
                float x = at.x - 100 - f * (at.x - anchor.x - 300);
                c.line(x, Ground - 20 - float(k % 4) * 40, x + 60, Ground - 20 - float(k % 4) * 40, 4, Color(0.6f, 0.85f, 1, 0.6f));
            }
        }
    }

    // The boss's health, along the bottom of the screen.
    void bossBar(Canvas@ c)
    {
        for (uint i = 0; i < enemies.length(); i++)
        {
            Enemy@ e = enemies[i];
            if (!e.boss) continue;
            array<string> names = { "", "", "", "", "", "", "", "", "CAPTAIN CISTERN", "MADAME POTPOURRI", "THE GRIZZLY PLUMBER",
                                    "SEWER CROC-O-CLEAN", "CAPTAIN ZERO-G", "LORD FLUSHINGTON" };
            float left = clamp(e.health / e.most, 0, 1);
            float x = 340, y = 650, w = 600;
            c.roundRect(x - 4, y - 4, w + 8, 30, 15, Art::Ink);
            c.roundRect(x, y, w, 22, 11, Color(0.25f, 0.1f, 0.1f));
            if (left > 0) c.roundRect(x, y, w * left, 22, 11, e.shown > 0 && fraction(levelTime * 10) < 0.5f ? Color(1, 1, 1) : Art::Plunger);
            c.roundRect(x + 6, y + 3, w * left - 12 > 0 ? w * left - 12 : 0.0f, 6, 3, Color(1, 1, 1, 0.3f));
            Art::pixels(c, pixel, names[uint(e.foe)], 640, y - 30, Art::Gold, AlignCenter, 2);
            string hint = "";
            if (e.foe == Cistern) hint = "HIT HIS FLOAT VALVE!";
            else if (e.foe == Potpourri) hint = e.cloud > 0.5f ? "HER CLOUD BLOWS TURDS BACK: BEAN BOMB IT!" : "CLOUD GONE: HIT HER NOW!";
            else if (e.foe == Grizzly) hint = "DROP THE OUTHOUSE ON HIM!";
            else if (e.foe == Croc) hint = "FILL HIS MOUTH WHEN IT OPENS!";
            else if (e.foe == ZeroG) hint = "HIT HIS BACK!";
            else if (e.foe == Flushington) hint = e.phase == 3 ? "STOP HIM BEFORE HE REACHES HIS PIPE!" : "";
            if (hint != "" && fraction(levelTime * 0.5f) < 0.8f) Art::pixels(c, tiny, hint, 640, y + 34, Art::Cream, AlignCenter, 2);
            return;
        }
    }
}
